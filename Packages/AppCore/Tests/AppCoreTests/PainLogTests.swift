@testable import AppCore
import Foundation
import Testing

/// The pain log in the wellness scope (docs/PAIN_LOG.md): referral, load management and the 3/10 guard,
/// never an exercise for the pain, never a diagnosis.
struct PainLogTests {
    let now = Date(timeIntervalSince1970: 1_795_870_800)
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func day(_ offset: Int) -> Date { now.addingTimeInterval(Double(offset) * 86_400) }

    private func entry(_ region: BodyRegion = .ankle, level: Int, onset: PainOnset = .gradual, daysAgo: Int = 0,
                       sinceDaysAgo: Int? = nil, flags: Set<PainQuestion> = [], asked: Bool = true) -> PainEntry {
        PainEntry(region: region, level: level, onset: onset, since: day(-(sinceDaysAgo ?? daysAgo)), recordedAt: day(-daysAgo),
                  flags: flags, asked: asked)
    }

    private func makeLog(_ entries: PainEntry...) -> PainLog {
        var log = PainLog()
        for e in entries { log.add(e, now: now, calendar: calendar) }
        return log
    }

    private func rule(_ e: PainEntry, in log: PainLog? = nil) -> PainRule {
        (log ?? makeLog(e)).assess(e, now: now, calendar: calendar).rule
    }

    private func advice(_ type: TrainingType) -> TrainingAdvice {
        TrainingAdvice(type: type, reasons: ["schedule reason"], tip: L10n.s.warmUpTip)
    }

    // MARK: Red flags, one by one (PAIN.md 1.2)

    /// A region where the question is asked, so each flag is tested where the screen shows it.
    private func region(asking question: PainQuestion) -> BodyRegion {
        BodyRegion.allCases.first { PainQuestion.questions(for: $0).contains(question) }!
    }

    @Test func everyQuestionIsAskedSomewhereAndAreaSpecificOnesOnlyThere() {
        for question in PainQuestion.allCases {
            #expect(BodyRegion.allCases.contains { PainQuestion.questions(for: $0).contains(question) }, "\(question)")
        }
        let asking: (PainQuestion) -> Set<BodyRegion> = { q in Set(BodyRegion.allCases.filter { PainQuestion.questions(for: $0).contains(q) }) }
        #expect(asking(.bonyTenderness) == [.ankle, .knee])
        #expect(asking(.kneeBend) == [.knee])
        #expect(asking(.saddleNumbness) == [.lowerBack])
        #expect(asking(.calfKick) == [.calf])
        #expect(asking(.chestPain) == Set(BodyRegion.allCases))
        #expect(asking(.headKnock) == Set(BodyRegion.allCases))
        #expect(asking(.cannotWalk) == Set(BodyRegion.allCases))
        let codes = Set(PainQuestion.allCases.map(\.code))
        #expect(codes == ["R1", "R2", "R3", "R4", "R5", "R6", "R7", "R8", "R10"])
    }

    @Test func emergencyItemsR5AndR8CallForHelpNow() {
        for question in [PainQuestion.saddleNumbness, .chestPain] {
            let e = entry(region(asking: question), level: 3, flags: [question])
            let result = makeLog(e).result(for: e, now: now, calendar: calendar, language: .en, country: "DE")
            #expect(result.rule == .emergency, "\(question)")
            #expect(result.emergencyNumbers == ["112"])
            #expect(result.showsEmergencyCall)
            #expect(result.offersClearance)
            #expect(result.lines.joined().contains("112"))
        }
    }

    @Test func referralItemsSendToADoctorOrPhysio() {
        let referral: [PainQuestion] = [.cannotWalk, .bonyTenderness, .kneeBend, .popSwelling, .lockingGivingWay, .numbness,
                                        .systemic, .calfKick]
        for question in referral {
            let e = entry(region(asking: question), level: 2, flags: [question])
            let result = makeLog(e).result(for: e, now: now, calendar: calendar)
            #expect(result.rule == .referral, "\(question)")
            #expect(!result.showsEmergencyCall)
            #expect(result.offersClearance)
            #expect(result.lines.first?.contains(question.label(in: .en)) == true, "\(question)")
        }
    }

    @Test func todayItemsAskForACheckToday() {
        for question in PainQuestion.allCases where !question.isEmergency && question != .headKnock && question != .hardImpact {
            let e = entry(region(asking: question), level: 5, flags: [question])
            let lines = makeLog(e).result(for: e, now: now, calendar: calendar).lines
            #expect(lines.contains(L10n.pain(.en).referralToday) == question.isToday, "\(question)")
        }
    }

    @Test func hardFallOrCollisionRefersFromFourOutOfTen() {
        let light = entry(.knee, level: 3, flags: [.hardImpact])
        let hard = entry(.knee, level: 4, flags: [.hardImpact])
        #expect(rule(light) == .mild)
        #expect(rule(hard) == .referral)
    }

    @Test func aKnockToTheHeadStopsEverySuggestion() {
        let e = entry(.hamstring, level: 1, flags: [.headKnock])
        let log = makeLog(e)
        let a = log.assess(e, now: now, calendar: calendar)
        #expect(a.rule == .headKnock)
        #expect(a.blocksAllSuggestions)
        let gate = log.extrasGate(now: now, calendar: calendar)
        #expect(gate.count == BodyRegion.allCases.count)
        #expect(gate.values.allSatisfy { $0 == 10 })
        let result = log.result(for: e, now: now, calendar: calendar)
        let en = L10n.pain(.en)
        #expect(result.lines == [en.headKnockBody, en.headKnockTimeline, en.headKnockSigns])
    }

    /// C19: the head-knock text carries the guideline's timeline and warning signs, never a go-ahead; only text changed.
    @Test func theHeadKnockTextGivesTheTimelineAndTheWarningSignsButNoClearance() {
        let needles: [AppLanguage: (timeline: [String], never: [String])] = [
            .en: (["24 hours", "14 days", "day 21", "28 days", "Grassroots", "doctor or physio decides"], ["you can play", "you may play", "safe to play", "cleared to"]),
            .cs: (["24 hodin", "14 dnech", "21. den", "28 dní", "Grassroots", "Rozhoduje lékař"], ["můžeš hrát", "smíš hrát", "bezpečné hrát"]),
            .de: (["24 Stunden", "14 Tagen", "Tag 21", "28 Tage", "Grassroots", "entscheidet"], ["du kannst spielen", "du darfst spielen"]),
            .fr: (["24 heures", "14 jours", "jour 21", "28 jours", "Grassroots", "décide"], ["tu peux jouer"]),
            .es: (["24 horas", "14 días", "día 21", "28 días", "Grassroots", "Lo decide"], ["puedes jugar"]),
            .pl: (["24 godziny", "14 dniach", "dniu 21", "28 dni", "Grassroots", "Decyduje"], ["możesz grać"]),
        ]
        for language in AppLanguage.allCases {
            let s = L10n.pain(language)
            let timeline = s.headKnockTimeline
            for needle in needles[language]?.timeline ?? [] { #expect(timeline.contains(needle), "\(language): \(needle)") }
            let all = [s.headKnockBody, timeline, s.headKnockSigns, s.dayHeadKnock, s.statusHeadKnock].joined(separator: " ").lowercased()
            for phrase in needles[language]?.never ?? [] { #expect(!all.contains(phrase.lowercased()), "\(language): \(phrase)") }
            #expect(s.headKnockSigns.count > 150, "\(language)")
        }
    }

    /// Another yes answer makes the area a referral, but Today still says "no training" as for the knock alone,
    /// not only "recovery only until then".
    @Test func aKnockToTheHeadWithAnotherYesStillSaysNoTraining() {
        let e = entry(.ankle, level: 5, flags: [.cannotWalk, .headKnock])
        let log = makeLog(e)
        #expect(log.assess(e, now: now, calendar: calendar).rule == .referral)
        let effect = log.dayEffect(now: now, calendar: calendar, language: .en)
        #expect(effect.blocksAllSuggestions)
        #expect(effect.reasons == [L10n.pain(.en).dayReferral("Ankle"), L10n.pain(.en).dayHeadKnock])
        let adjusted = log.adjust(advice(.main), now: now, calendar: calendar, language: .en)
        #expect(adjusted.reasons.contains(L10n.pain(.en).dayHeadKnock))
    }

    /// "Football Buddy won't suggest any training until then": no day of the week plan suggests anything,
    /// not only today. Plain pain and a cleared entry leave the week plan as it is.
    @Test func anEmergencyOrAKnockToTheHeadEmptiesTheWholeWeekPlan() {
        let week = (0..<7).map { offset in
            PlannedDay(day: day(offset), isMatchDay: false, matchLabel: nil, matchDayCode: nil, teamSessions: [],
                       suggestions: [ActivitySuggestion(day: day(offset), kind: .intervals, minutes: 30, reason: "plan")],
                       logged: [], note: nil)
        }
        for flag in [PainQuestion.headKnock, .chestPain] {
            let gated = makeLog(entry(.other, level: 2, flags: [flag])).gate(week, now: now, calendar: calendar)
            #expect(gated.count == 7)
            #expect(gated.allSatisfy { $0.suggestions.isEmpty })
        }
        #expect(makeLog(entry(.hamstring, level: 5)).gate(week, now: now, calendar: calendar).allSatisfy { $0.suggestions.count == 1 })
        var cleared = makeLog(entry(.other, level: 2, flags: [.headKnock]))
        cleared.clear(cleared.entries[0].id, now: now)
        #expect(cleared.gate(week, now: now, calendar: calendar).allSatisfy { $0.suggestions.count == 1 })
    }

    @Test func sevenOutOfTenIsAReferralR9() {
        let e = entry(.groin, level: 7)
        let result = makeLog(e).result(for: e, now: now, calendar: calendar)
        #expect(result.rule == .referral)
        #expect(result.lines.first?.contains(L10n.pain(.en).flagSevere) == true)
    }

    @Test func painRisingTwoEntriesRunningIsAReferralR9() {
        let first = entry(.calf, level: 1, daysAgo: 4)
        let second = entry(.calf, level: 3, daysAgo: 2, sinceDaysAgo: 4)
        let third = entry(.calf, level: 5, daysAgo: 0, sinceDaysAgo: 4)
        let log = makeLog(first, second, third)
        let a = log.assess(third, now: now, calendar: calendar)
        #expect(a.rising)
        #expect(a.rule == .referral)
        #expect(log.assess(second, now: now, calendar: calendar).rule == .restArea)
    }

    /// "Worse than the last entry" and "two entries running" stay inside the current episode: an episode that
    /// ended weeks ago is not the last entry of a new one.
    @Test func theTrendComparesWithinTheCurrentEpisodeOnly() {
        let old = [entry(.calf, level: 1, daysAgo: 34), entry(.calf, level: 3, daysAgo: 30, sinceDaysAgo: 34)]
        let fresh = entry(.calf, level: 5, daysAgo: 0)
        let a = makeLog(old[0], old[1], fresh).assess(fresh, now: now, calendar: calendar)
        #expect(a.trend == .first)
        #expect(!a.rising)
        #expect(a.rule == .restArea)

        let start = entry(.calf, level: 3, daysAgo: 3)
        let later = entry(.calf, level: 5, daysAgo: 0, sinceDaysAgo: 3)
        let b = makeLog(old[0], start, later).assess(later, now: now, calendar: calendar)
        #expect(b.trend == .worse)
        #expect(!b.rising)
        #expect(b.rule == .restArea)
    }

    @Test func aNegativeScreenNeverReassuresAfterAYes() {
        let reassurance = ["nothing on the safety list", "it's fine", "nothing serious", "don't worry", "probably", "usual plan"]
        for question in PainQuestion.allCases where question != .hardImpact {
            let e = entry(region(asking: question), level: 4, flags: [question])
            let text = makeLog(e).result(for: e, now: now, calendar: calendar).lines.joined(separator: " ").lowercased()
            for phrase in reassurance {
                #expect(!text.contains(phrase), "\(question): \(phrase)")
            }
        }
        let clean = entry(.ankle, level: 2)
        let lines = makeLog(clean).result(for: clean, now: now, calendar: calendar).lines
        #expect(lines.last == L10n.pain(.en).negativeScreen)
    }

    // MARK: Decision table (PAIN.md 5.2)

    @Test func decisionTableRows() {
        #expect(rule(entry(.lowerBack, level: 2, flags: [.saddleNumbness, .numbness])) == .emergency, "row 1 wins over row 2")
        #expect(rule(entry(.knee, level: 2, flags: [.kneeBend])) == .referral, "row 2")
        #expect(rule(entry(.knee, level: 2, flags: [.headKnock, .numbness])) == .referral, "row 2 before row 3")
        #expect(rule(entry(.hip, level: 2, flags: [.headKnock])) == .headKnock, "row 3")
        #expect(rule(entry(.hamstring, level: 5, onset: .sudden, daysAgo: 0, sinceDaysAgo: 1)) == .suddenRecent, "row 4")
        #expect(rule(entry(.hamstring, level: 5, onset: .sudden, daysAgo: 0, sinceDaysAgo: 6)) == .restArea, "row 4 only 72 h")
        #expect(rule(entry(.hamstring, level: 3, onset: .sudden, daysAgo: 0, sinceDaysAgo: 1)) == .mild, "row 4 needs 4/10")
        #expect(rule(entry(.groin, level: 8)) == .referral, "row 5 = R9")
        #expect(rule(entry(.groin, level: 5)) == .restArea, "row 6, 4-6/10")
        #expect(rule(entry(.groin, level: 2)) == .mild, "row 7")
        #expect(rule(entry(.groin, level: 0)) == .painFree, "row 10")
    }

    @Test func worseTrendAndAMorningThatDidNotSettleAreRow6() {
        let before = entry(.knee, level: 1, daysAgo: 2)
        let worse = entry(.knee, level: 3, daysAgo: 0, sinceDaysAgo: 2)
        #expect(rule(worse, in: makeLog(before, worse)) == .restArea)

        let mild = entry(.knee, level: 2, daysAgo: 1)
        var unsettled = makeLog(mild)
        unsettled.recordMorningCheck(region: .knee, settled: false, now: now, calendar: calendar)
        #expect(rule(mild, in: unsettled) == .restArea)
        var settled = makeLog(mild)
        settled.recordMorningCheck(region: .knee, settled: true, now: now, calendar: calendar)
        #expect(rule(mild, in: settled) == .mild)
    }

    @Test func row9PersistentPainSuggestsAPhysioWithoutBlocking() {
        let long = entry(.lowerBack, level: 2, daysAgo: 0, sinceDaysAgo: 15)
        let a = makeLog(long).assess(long, now: now, calendar: calendar)
        #expect(a.persistent)
        #expect(a.rule == .mild)

        let episodes = [entry(.calf, level: 2, daysAgo: 40), entry(.calf, level: 0, daysAgo: 35, sinceDaysAgo: 40),
                        entry(.calf, level: 2, daysAgo: 20), entry(.calf, level: 0, daysAgo: 15, sinceDaysAgo: 20),
                        entry(.calf, level: 1, daysAgo: 0)]
        var repeated = PainLog()
        for e in episodes { repeated.add(e, now: now, calendar: calendar) }
        let third = repeated.assess(episodes[4], now: now, calendar: calendar)
        #expect(third.persistent)
        let lines = PainLog.result(third, language: .en).lines
        #expect(lines.contains(L10n.pain(.en).persistentLine(BodyRegion.calf.title(in: .en))))
    }

    // MARK: Load management

    @Test func mildPainMakesTheDayOneStepLighter() {
        let log = makeLog(entry(.ankle, level: 2))
        let adjusted = log.adjust(advice(.main), now: now, calendar: calendar, language: .en)
        #expect(adjusted.type == .moderate)
        #expect(adjusted.reasons.first == L10n.pain(.en).dayMild("Ankle", 2))
        #expect(adjusted.reasons.contains("schedule reason"))
        #expect(adjusted.tip == L10n.pain(.en).footer)
        #expect(log.extrasGate(now: now, calendar: calendar) == [.ankle: 2])
    }

    @Test func fourOutOfTenAnywhereLeavesRecoveryOnly() {
        for level in 4...6 {
            let log = makeLog(entry(.hip, level: level))
            let adjusted = log.adjust(advice(.main), now: now, calendar: calendar, language: .en)
            #expect(adjusted.type == .recovery)
            #expect(adjusted.reasons == [L10n.pain(.en).dayRest("Hip", level)])
            #expect(adjusted.reasons.first?.contains("professional") == true)
            #expect(log.extrasGate(now: now, calendar: calendar) == [.hip: level])
        }
    }

    @Test func referralAndEmergencyLeaveRecoveryOnly() {
        let referral = makeLog(entry(.knee, level: 1, flags: [.popSwelling]))
        let effect = referral.dayEffect(now: now, calendar: calendar, language: .en)
        #expect(effect.ceiling == .recovery)
        #expect(!effect.blocksAllSuggestions)
        #expect(referral.extrasGate(now: now, calendar: calendar) == [.knee: 10])

        let emergency = makeLog(entry(.other, level: 1, flags: [.chestPain]))
        let urgent = emergency.dayEffect(now: now, calendar: calendar, language: .en)
        #expect(urgent.ceiling == .recovery)
        #expect(urgent.blocksAllSuggestions)
        #expect(urgent.reasons == [L10n.pain(.en).dayEmergency])
    }

    @Test func aPlannerThatAlreadySaidRecoveryKeepsItsReasons() {
        let sore = makeLog(entry(.knee, level: 5))
        let adjusted = sore.adjust(advice(.recovery), now: now, calendar: calendar, language: .en)
        #expect(adjusted.type == .recovery)
        #expect(adjusted.reasons == [L10n.pain(.en).dayRest("Knee", 5), "schedule reason"])
    }

    @Test func matchDayWithPain() {
        let sore = makeLog(entry(.ankle, level: 5))
        let adjusted = sore.adjust(advice(.matchDay), now: now, calendar: calendar, language: .en)
        #expect(adjusted.type == .recovery)
        #expect(adjusted.reasons.last == L10n.pain(.en).dayMatch)

        let mild = makeLog(entry(.ankle, level: 2))
        #expect(mild.adjust(advice(.matchDay), now: now, calendar: calendar, language: .en).type == .matchDay)
    }

    /// S8 (decided 4 Dec 2026): mild pain on a day that cannot get lighter keeps the day and drops "one step lighter";
    /// before a match the player talks to the coach.
    @Test func mildPainOnADayThatStaysDropsTheStepAndTalksToTheCoach() {
        let s = L10n.pain(.en)
        let mild = makeLog(entry(.ankle, level: 2))
        let match = mild.adjust(advice(.matchDay), now: now, calendar: calendar, language: .en)
        #expect(match.type == .matchDay)
        #expect(match.reasons == [s.dayMildKept("Ankle", 2), s.dayMatch, "schedule reason"])
        let dayBefore = mild.adjust(advice(.activation), now: now, calendar: calendar, language: .en)
        #expect(dayBefore.type == .activation)
        #expect(dayBefore.reasons == [s.dayMildKept("Ankle", 2), s.dayMatchTomorrow, "schedule reason"])
        let recovery = mild.adjust(advice(.recovery), now: now, calendar: calendar, language: .en)
        #expect(recovery.type == .recovery)
        #expect(recovery.reasons == [s.dayMildKept("Ankle", 2), "schedule reason"])
        // A day that does get lighter still says so.
        let light = mild.adjust(advice(.light), now: now, calendar: calendar, language: .en)
        #expect(light.type == .recovery)
        #expect(light.reasons == [s.dayMild("Ankle", 2), "schedule reason"])
        #expect(s.dayMildKept("Ankle", 2) == "Pain log, Ankle 2/10: no extras that load it. Stop anything that takes it above 3/10.")
        #expect(s.dayMatchTomorrow == "Match tomorrow: talk to your coach before you play.")
        for language in AppLanguage.allCases {
            let p = L10n.pain(language)
            #expect(p.dayMildKept("X", 2) != p.dayMild("X", 2), "\(language)")
            #expect(p.dayMatchTomorrow != p.dayMatch, "\(language)")
        }
    }

    /// S8 addendum (Martin, 4 Dec 2026): the kept days are exactly the planner's types that cannot get lighter, and on
    /// them a mild entry's result screen and status say what the day's line says, never "lighter".
    @Test func mildPainScreensFollowADayThatStays() {
        for type in TrainingType.allCases {
            #expect((PainKeptDay(planned: type) != nil) == (type.oneStepDown == type), "\(type)")
        }
        #expect(PainKeptDay(planned: .matchDay) == .matchDay)
        #expect(PainKeptDay(planned: .activation) == .dayBeforeMatch)
        #expect(PainKeptDay(planned: .recovery) == .recovery)

        let e = entry(.ankle, level: 2)
        let log = makeLog(e)
        #expect(log.keptDay(planned: .matchDay, now: now, calendar: calendar) == .matchDay)
        #expect(log.keptDay(planned: .main, now: now, calendar: calendar) == nil)
        // Another area at 4/10 or more leaves the day at recovery.
        #expect(makeLog(e, entry(.lowerBack, level: 5)).keptDay(planned: .main, now: now, calendar: calendar) == .recovery)

        let s = L10n.pain(.en)
        let match = log.result(for: e, now: now, calendar: calendar, language: .en, keptDay: .matchDay)
        #expect(match.rule == .mild)
        #expect(match.title == s.mildCoachTitle)
        #expect(Array(match.lines.prefix(3)) == [s.mildKeptBody("Ankle", 2), s.dayMatch, s.guardLine])
        let dayBefore = log.result(for: e, now: now, calendar: calendar, language: .en, keptDay: .dayBeforeMatch)
        #expect(dayBefore.title == s.mildCoachTitle)
        #expect(Array(dayBefore.lines.prefix(3)) == [s.mildKeptBody("Ankle", 2), s.dayMatchTomorrow, s.guardLine])
        let recovery = log.result(for: e, now: now, calendar: calendar, language: .en, keptDay: .recovery)
        #expect(recovery.title == s.mildKeptTitle)
        #expect(Array(recovery.lines.prefix(2)) == [s.mildKeptBody("Ankle", 2), s.guardLine])
        // A day that gets lighter keeps today's texts.
        let lighter = log.result(for: e, now: now, calendar: calendar, language: .en)
        #expect(lighter.title == s.mildTitle)
        #expect(lighter.lines.first == s.mildBody("Ankle", 2))
        #expect(s.mildKeptBody("Ankle", 2) == "Ankle: 2/10. Today's suggestion stays the same, and extras that load this area are left out.")

        #expect(PainLog.status(.mild, keptDay: .matchDay, language: .en) == "Talk to your coach, stop above 3/10")
        #expect(PainLog.status(.mild, keptDay: .dayBeforeMatch, language: .en) == s.statusMildCoach)
        #expect(PainLog.status(.mild, keptDay: .recovery, language: .en) == "No extras that load it, stop above 3/10")
        #expect(PainLog.status(.mild, language: .en) == s.statusMild)
        #expect(PainLog.status(.restArea, keptDay: .matchDay, language: .en) == s.statusRest)
        // A referral's result ignores the kept day.
        let referral = entry(.knee, level: 2, flags: [.popSwelling])
        #expect(makeLog(referral).result(for: referral, now: now, calendar: calendar, language: .en, keptDay: .matchDay).title
                == s.referralTitle)

        let lighterWord: [AppLanguage: String] = [.en: "lighter", .cs: "lehč", .de: "leicht", .fr: "lég", .es: "suave", .pl: "lż"]
        for language in AppLanguage.allCases {
            let p = L10n.pain(language)
            let word = lighterWord[language] ?? "missing"
            #expect(p.mildTitle.lowercased().contains(word) || p.statusMild.lowercased().contains(word), "\(language): probe word")
            for text in [p.mildKeptTitle, p.mildCoachTitle, p.mildKeptBody("X", 2), p.statusMildKept, p.statusMildCoach] {
                #expect(!text.lowercased().contains(word), "\(language): \(text)")
            }
        }
    }

    @Test func theWorstAreaDecidesTheDayAndEveryAreaIsNamed() {
        let log = makeLog(entry(.ankle, level: 2), entry(.lowerBack, level: 5))
        let adjusted = log.adjust(advice(.moderate), now: now, calendar: calendar, language: .en)
        #expect(adjusted.type == .recovery)
        #expect(adjusted.reasons == [L10n.pain(.en).dayRest("Lower back", 5), L10n.pain(.en).dayMildKept("Ankle", 2)])
        #expect(log.extrasGate(now: now, calendar: calendar) == [.ankle: 2, .lowerBack: 5])
    }

    @Test func nothingLoggedChangesNothing() {
        let empty = PainLog()
        #expect(empty.adjust(advice(.main), now: now, calendar: calendar) == advice(.main))
        #expect(empty.extrasGate(now: now, calendar: calendar).isEmpty)
        let gone = makeLog(entry(.ankle, level: 3, daysAgo: 2), entry(.ankle, level: 0, daysAgo: 0, sinceDaysAgo: 2))
        #expect(gone.adjust(advice(.main), now: now, calendar: calendar) == advice(.main))
        #expect(gone.extrasGate(now: now, calendar: calendar).isEmpty)
    }

    @Test func plainPainGoesStaleButAYesAnswerWaitsForAProfessional() {
        let stale = makeLog(entry(.ankle, level: 3, daysAgo: PainLog.staleAfterDays))
        #expect(stale.assessments(now: now, calendar: calendar).isEmpty)
        #expect(stale.stale(now: now, calendar: calendar).map(\.region) == [.ankle])

        let flagged = entry(.ankle, level: 3, daysAgo: 30, flags: [.cannotWalk])
        var waiting = makeLog(flagged)
        #expect(waiting.assessments(now: now, calendar: calendar).map(\.rule) == [.referral])
        waiting.clear(flagged.id, now: now)
        #expect(waiting.assessments(now: now, calendar: calendar).isEmpty)
    }

    @Test func clearanceLiftsTheReferralButNotTheLoadManagement() {
        let e = entry(.knee, level: 5, flags: [.numbness])
        var log = makeLog(e)
        log.clear(e.id, now: now)
        let cleared = log.assess(log.latest(.knee)!, now: now, calendar: calendar)
        #expect(cleared.rule == .restArea)
        #expect(log.extrasGate(now: now, calendar: calendar) == [.knee: 5])
        let lines = PainLog.result(cleared, language: .en).lines
        #expect(lines.last == L10n.pain(.en).clearedLine)
    }

    // MARK: Asking the questions again

    @Test func questionsComeForANewEpisodeAndEveryRise() {
        var log = PainLog()
        #expect(log.needsQuestions(region: .ankle, level: 2, now: now, calendar: calendar))
        #expect(!log.needsQuestions(region: .ankle, level: 0, now: now, calendar: calendar))
        log.add(entry(.ankle, level: 3, daysAgo: 1, flags: [.bonyTenderness]), now: now, calendar: calendar)
        #expect(log.needsQuestions(region: .ankle, level: 4, now: now, calendar: calendar))
        #expect(!log.needsQuestions(region: .ankle, level: 3, now: now, calendar: calendar))
        #expect(!log.needsQuestions(region: .ankle, level: 1, now: now, calendar: calendar))

        let update = log.prepared(entry(.ankle, level: 1, sinceDaysAgo: 1, asked: false), now: now, calendar: calendar)
        #expect(update.flags == [.bonyTenderness])
        log.add(update, now: now, calendar: calendar)
        #expect(log.assess(update, now: now, calendar: calendar).rule == .referral)

        let draft = log.draft(region: .ankle, now: now, calendar: calendar)
        #expect(draft.since == day(-1))
        #expect(draft.level == 1)
    }

    /// A hard fall refers from 4/10; an update to a lower level without the questions keeps the referral
    /// until the player clears it or answers again (docs/PAIN_LOG.md).
    @Test func aLowerUpdateKeepsTheHardFallReferral() {
        var log = makeLog(entry(.knee, level: 5, daysAgo: 1, flags: [.hardImpact]))
        let update = log.prepared(entry(.knee, level: 3, sinceDaysAgo: 1, asked: false), now: now, calendar: calendar)
        log.add(update, now: now, calendar: calendar)

        #expect(log.assess(update, now: now, calendar: calendar).rule == .referral)
        let knee = log.extrasGate(now: now, calendar: calendar)[.knee], locked: Int? = 10
        #expect(knee == locked)

        let answeredAgain = entry(.knee, level: 3, sinceDaysAgo: 1, flags: [.hardImpact])
        log.add(answeredAgain, now: now, calendar: calendar)
        #expect(log.assess(answeredAgain, now: now, calendar: calendar).rule == .mild)
    }

    /// S6 (decided 4 Dec 2026, PAIN.md 5.2 row 4): a sudden pain gets the safety questions once more at the first update
    /// two days or more after they were first answered, also at the same or a lower level.
    @Test func suddenPainAsksTheQuestionsAgainAfterTwoDays() {
        var log = makeLog(entry(.ankle, level: 5, onset: .sudden, daysAgo: 2))
        #expect(log.needsQuestions(region: .ankle, level: 5, now: now, calendar: calendar))
        #expect(log.needsQuestions(region: .ankle, level: 3, now: now, calendar: calendar))
        #expect(!log.needsQuestions(region: .ankle, level: 0, now: now, calendar: calendar))
        // One day after the first answers: not yet.
        #expect(!log.needsQuestions(region: .ankle, level: 5, now: day(-1), calendar: calendar))
        // An update in between that skipped the questions does not count.
        let update = log.prepared(entry(.ankle, level: 5, onset: .sudden, daysAgo: 1, sinceDaysAgo: 2, asked: false), now: day(-1),
                                  calendar: calendar)
        log.add(update, now: now, calendar: calendar)
        #expect(log.needsQuestions(region: .ankle, level: 4, now: now, calendar: calendar))
        // Answered again: once per episode.
        log.add(entry(.ankle, level: 4, onset: .sudden, daysAgo: 0, sinceDaysAgo: 2), now: now, calendar: calendar)
        #expect(!log.needsQuestions(region: .ankle, level: 4, now: day(3), calendar: calendar))
    }

    @Test func gradualPainKeepsItsAnswersAtTheSameLevel() {
        let log = makeLog(entry(.knee, level: 5, daysAgo: 3))
        #expect(!log.needsQuestions(region: .knee, level: 5, now: now, calendar: calendar))
        #expect(log.needsQuestions(region: .knee, level: 6, now: now, calendar: calendar))
    }

    /// The two days count from the current episode's first answers: an earlier episode that ended does not count.
    @Test func theTwoDaysCountFromTheEpisodesFirstAnswers() {
        let log = makeLog(entry(.calf, level: 4, onset: .sudden, daysAgo: 6),
                          entry(.calf, level: 0, onset: .sudden, daysAgo: 4, sinceDaysAgo: 6),
                          entry(.calf, level: 3, onset: .sudden, daysAgo: 1))
        #expect(!log.needsQuestions(region: .calf, level: 3, now: now, calendar: calendar))
        #expect(log.needsQuestions(region: .calf, level: 3, now: day(1), calendar: calendar))
    }

    // MARK: The 3/10 guard and the next-morning check

    /// The latest morning answer counts: "back to how it was" after an earlier "no, worse" lifts the rest.
    @Test func theLatestMorningAnswerCounts() {
        let sore = entry(.calf, level: 2, daysAgo: 3)
        var log = makeLog(sore)
        log.recordMorningCheck(region: .calf, settled: false, now: day(-2), calendar: calendar)
        #expect(rule(sore, in: log) == .restArea)
        log.recordMorningCheck(region: .calf, settled: true, now: day(-1), calendar: calendar)
        #expect(rule(sore, in: log) == .mild)
    }

    @Test func guidedRoutinesStopAboveThreeOutOfTen() {
        #expect(PainGuard.stopAbove == 3)
        #expect((0...3).allSatisfy { PainGuard.mayContinue(painNow: $0) })
        #expect((4...10).allSatisfy { !PainGuard.mayContinue(painNow: $0) })
    }

    @Test func theMorningAfterTrainingWithPainAsksWhetherItSettled() {
        let sore = entry(.calf, level: 2, daysAgo: 2)
        let trainedYesterday = [day(-1).addingTimeInterval(3600)]
        var log = makeLog(sore)
        #expect(log.morningChecksDue(trainedOn: trainedYesterday, now: now, calendar: calendar) == [.calf])
        #expect(log.morningChecksDue(trainedOn: [day(-3)], now: now, calendar: calendar).isEmpty)
        #expect(self.makeLog(entry(.calf, level: 2, daysAgo: 0)).morningChecksDue(trainedOn: trainedYesterday, now: now,
                                                                                calendar: calendar).isEmpty)
        log.recordMorningCheck(region: .calf, settled: false, now: now, calendar: calendar)
        #expect(log.morningChecksDue(trainedOn: trainedYesterday, now: now, calendar: calendar).isEmpty)
        let adjusted = log.adjust(advice(.main), now: now, calendar: calendar, language: .en)
        #expect(adjusted.type == .recovery)
        #expect(PainLog.result(log.assess(sore, now: now, calendar: calendar), language: .en).lines.first
                == L10n.pain(.en).restNotSettled("Calf or Achilles"))
    }

    // MARK: Storage, retention, backup

    @Test func entriesOlderThanAYearAreDropped() {
        var log = PainLog()
        log.add(entry(.knee, level: 2, daysAgo: 400), now: now, calendar: calendar)
        log.add(entry(.knee, level: 1, daysAgo: 10), now: now, calendar: calendar)
        #expect(log.entries.count == 1)
    }

    @Test func notesAreTrimmedAndCappedAndLevelsClamped() {
        let long = PainEntry(region: .other, level: 14, onset: .gradual, since: now, recordedAt: now,
                             note: "  " + String(repeating: "a", count: 300) + " ")
        #expect(long.level == 10)
        #expect(long.note?.count == PainEntry.noteLimit)
        #expect(PainEntry(region: .other, level: -2, onset: .gradual, since: now, recordedAt: now, note: "   ").note == nil)
    }

    @Test func aQuestionFromALaterVersionDoesNotLoseTheEntry() throws {
        let json = """
        {"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","region":"knee","level":3,"onset":"sudden","since":0,"recordedAt":0,
         "flags":["numbness","somethingNew"],"asked":true}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let e = try decoder.decode(PainEntry.self, from: Data(json.utf8))
        #expect(e.flags == [.numbness])
    }

    private func backup(pain: PainLog, consent: Date?) -> BackupContents {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.painLogConsent = consent
        var contents = BackupContents(createdAt: now, appVersion: "0.1.0", sessions: [], settings: settings,
                                      wellness: DemoData.wellness(now: now))
        contents.painLog = pain
        return contents
    }

    private func tags(_ data: Data) throws -> [UInt64] {
        var r = ByteReader(data.dropFirst(4))
        _ = try r.varint()
        var tags: [UInt64] = []
        while !r.isAtEnd {
            tags.append(try r.varint())
            _ = try r.bytes()
        }
        return tags
    }

    @Test func backupRoundTripWithThePainLog() throws {
        var pain = makeLog(entry(.ankle, level: 3, daysAgo: 1, flags: [.bonyTenderness]), entry(.knee, level: 2))
        pain.recordMorningCheck(region: .ankle, settled: true, now: now, calendar: calendar)
        let data = try BackupArchive.encode(backup(pain: pain, consent: now))
        #expect(try tags(data).contains(BackupArchive.Tag.painLog.rawValue))
        let (restored, _) = try BackupArchive.decode(data)
        #expect(restored.painLog == pain)
        #expect(restored.settings?.painLogConsent == now)
    }

    @Test func backupWithoutThePainLogHasNoSectionAndStillRestores() throws {
        let data = try BackupArchive.encode(backup(pain: PainLog(), consent: nil))
        #expect(try !tags(data).contains(BackupArchive.Tag.painLog.rawValue))
        let (restored, _) = try BackupArchive.decode(data)
        #expect(restored.painLog.isEmpty)
        #expect(restored.wellness == DemoData.wellness(now: now))
        #expect(BackupArchive.Tag.painLog.rawValue == 12)
    }

    /// S7: entries come in only under this iPhone's agreement or the one given on the restore screen; the date a backup
    /// carries never comes back.
    @Test func restoreTakesPainEntriesOnlyWithAnAgreement() {
        let phone = makeLog(entry(.knee, level: 2))
        let other = makeLog(entry(.ankle, level: 4, daysAgo: 3))
        var noConsent = AppSettings()
        noConsent.painLogConsent = nil

        let withBackupConsent = BackupMerge.mergePainLog(backup(pain: other, consent: day(-30)), phone: phone, settings: noConsent,
                                                         now: now, calendar: calendar)
        #expect(withBackupConsent.consent == nil)
        #expect(withBackupConsent.log == phone)

        let agreedOnRestore = BackupMerge.mergePainLog(backup(pain: other, consent: day(-30)), phone: phone, settings: noConsent,
                                                       agreedAt: now, now: now, calendar: calendar)
        #expect(agreedOnRestore.consent == now)
        #expect(Set(agreedOnRestore.log.entries.map(\.id)) == Set((phone.entries + other.entries).map(\.id)))

        let none = BackupMerge.mergePainLog(backup(pain: other, consent: nil), phone: phone, settings: noConsent,
                                            now: now, calendar: calendar)
        #expect(none.consent == nil)
        #expect(none.log == phone)

        var agreed = AppSettings()
        agreed.painLogConsent = day(-2)
        let merged = BackupMerge.mergePainLog(backup(pain: other, consent: nil), phone: phone, settings: agreed,
                                              agreedAt: now, now: now, calendar: calendar)
        #expect(merged.consent == day(-2))
        #expect(Set(merged.log.entries.map(\.id)) == Set((phone.entries + other.entries).map(\.id)))
        let again = merged.log.merged(with: other)
        #expect(again == merged.log)
    }

    /// The log keeps a year; an old backup must not bring older entries back until the next new entry trims them.
    @Test func restoreLeavesOutPainEntriesPastTheRetention() {
        let phone = makeLog(entry(.knee, level: 2))
        let recent = entry(.ankle, level: 3, daysAgo: 200)
        let expired = entry(.hip, level: 4, daysAgo: PainLog.retentionDays + 20)
        let old = PainLog(entries: [expired, recent], morningChecks: [
            PainMorningCheck(region: .hip, answeredAt: day(-(PainLog.retentionDays + 19)), settled: true),
        ])
        var agreed = AppSettings()
        agreed.painLogConsent = day(-400)

        let merged = BackupMerge.mergePainLog(backup(pain: old, consent: day(-400)), phone: phone, settings: agreed,
                                              now: now, calendar: calendar)

        #expect(Set(merged.log.entries.map(\.id)) == Set(phone.entries.map(\.id) + [recent.id]))
        #expect(merged.log.morningChecks.isEmpty)
    }

    @Test func backupSettingsKeepThisPhonesPainAgreement() {
        let phone = makeLog(entry(.knee, level: 2))
        var phoneSettings = AppSettings()
        phoneSettings.onboardingDone = true
        phoneSettings.painLogConsent = day(-5)
        let older = backup(pain: PainLog(), consent: nil)

        let replaced = BackupMerge.merge(older, existingSessionIDs: [], settings: phoneSettings, wellness: [], morningHRV: [],
                                         fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(replaced.settings.painLogConsent == day(-5))
        let pain = BackupMerge.mergePainLog(older, phone: phone, settings: replaced.settings, now: now, calendar: calendar)
        #expect(pain.consent == day(-5))
        #expect(pain.log == phone)

        // S7: the backup's settings never bring an agreement back.
        var fresh = AppSettings()
        fresh.painLogConsent = nil
        let withEntries = backup(pain: makeLog(entry(.ankle, level: 3)), consent: day(-30))
        let fromBackup = BackupMerge.merge(withEntries, existingSessionIDs: [], settings: fresh, wellness: [], morningHRV: [],
                                           fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(fromBackup.settings.painLogConsent == nil)
    }

    /// S7: the restore screen asks for the agreement when entries within the retention would come back to an iPhone
    /// without one.
    @Test func theRestoreScreenAsksForTheAgreementOnlyWhenEntriesWouldComeBack() {
        let entries = makeLog(entry(.ankle, level: 3, daysAgo: 10))
        #expect(BackupMerge.painRestoreNeedsConsent(entries, phoneConsent: nil, now: now, calendar: calendar))
        #expect(!BackupMerge.painRestoreNeedsConsent(entries, phoneConsent: day(-2), now: now, calendar: calendar))
        #expect(!BackupMerge.painRestoreNeedsConsent(PainLog(), phoneConsent: nil, now: now, calendar: calendar))
        let expired = PainLog(entries: [entry(.hip, level: 4, daysAgo: PainLog.retentionDays + 20)])
        #expect(!BackupMerge.painRestoreNeedsConsent(expired, phoneConsent: nil, now: now, calendar: calendar))
    }

    @Test func theRestoreScreenReadsOnlyThePainSection() throws {
        let pain = makeLog(entry(.ankle, level: 3, daysAgo: 1))
        #expect(try BackupArchive.painLog(BackupArchive.encode(backup(pain: pain, consent: now))) == pain)
        #expect(try BackupArchive.painLog(BackupArchive.encode(backup(pain: PainLog(), consent: nil))).isEmpty)
        #expect(throws: BackupError.notABackup) { _ = try BackupArchive.painLog(Data("not a backup".utf8)) }
    }

    @Test func csvExportHasEveryEntryAndEscapesNotes() {
        var e = entry(.ankle, level: 3, flags: [.numbness])
        e.note = "kick \"from\" behind"
        let csv = makeLog(e).csv()
        let lines = csv.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines[1].contains(",ankle,3,gradual,"))
        #expect(lines[1].contains("numbness"))
        #expect(lines[1].contains("\"kick \"\"from\"\" behind\""))
    }

    // MARK: Community never sees it

    @Test func nothingSharedWithTheCommunityCarriesPainData() throws {
        let profile = PlayerShareProfile(handle: "#Test")
        let week = SharedWeekStats.from([], playerID: profile.id, weekStart: now)
        for value in [try JSONEncoder().encode(profile), try JSONEncoder().encode(week)] {
            let text = String(decoding: value, as: UTF8.self).lowercased()
            for word in ["pain", "region", "flag", "sore", "level"] {
                #expect(!text.contains(word), "\(word) in \(text)")
            }
        }
    }

    // MARK: Words (PAIN.md 1.2 and 4.4)

    /// Word starts that must not appear in any pain text: treatment, healing, rehab, therapy, cure,
    /// relief of pain, diagnosis, and diagnosis names. "physio" words start differently on purpose.
    static let bannedStarts: [AppLanguage: [String]] = [
        .en: ["treat", "heal", "rehab", "therap", "cure", "curing", "relie", "diagnos", "sprain", "tear", "fracture", "broken",
              "tendin", "strain", "concussion", "inflamm", "injur"],
        .cs: ["léč", "léčb", "vyléč", "hoj", "zahoj", "rehab", "terap", "úlev", "ulev", "uzdrav", "diagnó", "diagno", "podvrt",
              "výron", "natrž", "zlomen", "otřes", "zánět", "zraněn"],
        .de: ["behandl", "heil", "reha", "therap", "linder", "diagnos", "kurier", "verstauch", "zerrung", "riss", "bruch",
              "gehirnerschütter", "entzünd", "verletz"],
        .fr: ["trait", "guér", "rééduc", "rehab", "thérap", "soulag", "diagnos", "entorse", "déchir", "fracture",
              "commotion", "tendinite", "inflamm", "bless"],
        .es: ["trat", "curar", "cura", "curación", "rehabilit", "terap", "alivi", "sanar", "diagnós", "diagnos", "esguince",
              "desgarr", "fractur", "conmoción", "tendinitis", "inflamac", "lesión", "lesion"],
        .pl: ["lecz", "wylecz", "rehabilit", "terap", "łagodz", "złagodz", "uśmierz", "diagnoz", "goj", "wyzdrow", "skręcen",
              "naderwa", "złaman", "wstrząś", "zapaleni", "kontuzj", "uraz"],
    ]

    /// Words that share a banned start: "health" is not "heal".
    static let allowedStarts = ["health"]
    /// Allowed only inside the two head-knock guideline texts: the guideline's title and "suspected skull fracture".
    static let guidelineStarts = ["concussion", "fractur", "zlomen", "złaman"]

    /// Phrases checked as substrings.
    static let bannedPhrases: [AppLanguage: [String]] = [
        .en: ["relieve pain", "pain relief", "you have a", "recover from injury", "prevent injury"],
        .cs: ["ulevit od bolesti", "tlumit bolest", "máš výron", "máš natržen"],
        .de: ["schmerzen lindern", "du hast eine"],
        .fr: ["soulager la douleur", "tu as une"],
        .es: ["aliviar el dolor", "tienes un esguince"],
        .pl: ["złagodzić ból", "masz skręcenie"],
    ]

    private static func words(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter }.map(String.init)
    }

    /// Every pain text a language can show: all fields, every question for every area, the area names
    /// and what the log writes for each rule.
    private func everyText(_ language: AppLanguage) -> [String] {
        var texts = LocalizationAuditTests.fields(of: L10n.pain(language)).values.flatMap { $0 }
        texts += BodyRegion.allCases.map { $0.title(in: language) }
        for e in sampleEntries() {
            let log = sampleLog(e)
            texts += log.result(for: e, now: now, calendar: calendar, language: language).lines
            texts.append(log.result(for: e, now: now, calendar: calendar, language: language).title)
            for type in [TrainingType.main, .matchDay, .activation] {
                let adjusted = log.adjust(TrainingAdvice(type: type, reasons: [], tip: ""), now: now, calendar: calendar,
                                          language: language)
                texts += adjusted.reasons + [adjusted.tip]
            }
            texts += PainRule.allCases.map { PainLog.status($0, language: language) }
            for kept in [PainKeptDay.matchDay, .dayBeforeMatch, .recovery] {
                let result = log.result(for: e, now: now, calendar: calendar, language: language, keptDay: kept)
                texts += result.lines + [result.title]
                texts += PainRule.allCases.map { PainLog.status($0, keptDay: kept, language: language) }
            }
        }
        return texts
    }

    /// One entry for every rule and every yes answer.
    private func sampleEntries() -> [PainEntry] {
        var entries = PainQuestion.allCases.map { entry(region(asking: $0), level: 5, flags: [$0]) }
        entries += [entry(.groin, level: 8), entry(.hip, level: 5), entry(.hip, level: 2), entry(.hip, level: 0),
                    entry(.hamstring, level: 5, onset: .sudden, sinceDaysAgo: 1), entry(.lowerBack, level: 2, sinceDaysAgo: 20)]
        return entries
    }

    private func sampleLog(_ e: PainEntry) -> PainLog {
        makeLog(e)
    }

    @Test func noBannedOrDiagnosisWordsInAnyLanguage() {
        for language in AppLanguage.allCases {
            let texts = everyText(language)
            #expect(texts.count > 150)
            let starts = (Self.bannedStarts[language] ?? []) + (Self.bannedStarts[.en] ?? []).filter { language != .en && $0.count > 5 }
            let s = L10n.pain(language)
            // C19: the guideline's own title and warning signs name "concussion" and a skull fracture; no other text may,
            // and these two texts may use no other banned word.
            let guideline = [s.headKnockTimeline, s.headKnockSigns]
            for text in texts {
                let allowed = Self.allowedStarts + (guideline.contains(text) ? Self.guidelineStarts : [])
                for word in Self.words(text) where !allowed.contains(where: { word.hasPrefix($0) }) {
                    for banned in starts where word.hasPrefix(banned) {
                        Issue.record("\(language): \"\(word)\" in: \(text)")
                    }
                }
                let lower = text.lowercased()
                for phrase in (Self.bannedPhrases[language] ?? []) + (forbiddenClaimPhrases[language] ?? []) where lower.contains(phrase) {
                    Issue.record("\(language): \"\(phrase)\" in: \(text)")
                }
            }
        }
    }

    @Test func everyLanguageHasEveryQuestionForEveryArea() {
        for language in AppLanguage.allCases {
            for region in BodyRegion.allCases {
                for question in PainQuestion.questions(for: region) {
                    let text = question.text(for: region, in: language)
                    #expect(text.count > 10 && text != question.text(for: region, in: language == .en ? .cs : .en),
                            "\(language) \(region) \(question)")
                }
            }
        }
    }

    /// S10 (decided 4 Dec 2026): the agreement and the Settings footer say the log is in the iPhone's backup too.
    @Test func theAgreementNamesTheIPhonesBackup() {
        let phrase: [AppLanguage: String] = [
            .en: "in your iPhone's backup", .cs: "v záloze tvého iPhonu", .de: "im Backup deines iPhones",
            .fr: "dans la sauvegarde de ton iPhone", .es: "en la copia de seguridad de tu iPhone",
            .pl: "w kopii zapasowej twojego iPhone'a",
        ]
        for language in AppLanguage.allCases {
            let s = L10n.pain(language)
            let expected = phrase[language] ?? "missing"
            #expect(s.consentWhere.contains(expected), "\(language): \(s.consentWhere)")
            #expect(s.settingsFooter.contains(expected), "\(language): \(s.settingsFooter)")
        }
    }

    // MARK: No exercise for a pain entry

    @Test func noPainAPIReturnsAnExercise() {
        // Nothing the pain log returns can hold an activity, a warm-up or a routine.
        let e = entry(.ankle, level: 2)
        let log = makeLog(e)
        let outputs: [Any] = [log, e, log.assess(e, now: now, calendar: calendar), log.result(for: e, now: now, calendar: calendar),
                              log.dayEffect(now: now, calendar: calendar), log.extrasGate(now: now, calendar: calendar),
                              log.areaFilter(now: now, calendar: calendar),
                              log.keptDay(planned: .matchDay, now: now, calendar: calendar) as Any]
        for output in outputs {
            for type in Self.types(in: output) {
                for word in ["Activity", "WarmUp", "FIFA", "Exercise", "Routine", "Workout", "Plan"] {
                    #expect(!type.contains(word), "\(type)")
                }
            }
        }

        // And no text it writes names one.
        for language in AppLanguage.allCases {
            var names = ActivityKind.allCases.map { $0.title(in: language).lowercased() }
            names += L10n.strings(language).warmUpExercises.flatMap { $0 }.map { $0.lowercased() }
            names += ["fifa", "11+", "nordic", "nordick", "nordisch", "nordiq", "nórdic", "nordyck", "copenhag", "kodaň",
                      "kopenhag", "routine", "rutin", "programme", "program"]
            for e in sampleEntries() {
                let log = sampleLog(e)
                var texts = log.result(for: e, now: now, calendar: calendar, language: language).lines
                let adjusted = log.adjust(TrainingAdvice(type: .main, reasons: [], tip: ""), now: now, calendar: calendar,
                                          language: language)
                texts += adjusted.reasons + [adjusted.tip]
                let text = texts.joined(separator: " ").lowercased()
                for name in names where name.count > 3 && text.contains(name) {
                    Issue.record("\(language) \(e.region) \(e.level): names \"\(name)\"")
                }
            }
        }
    }

    private static func types(in value: Any) -> [String] {
        let mirror = Mirror(reflecting: value)
        var result = [String(describing: mirror.subjectType)]
        for child in mirror.children {
            result += types(in: child.value)
        }
        return result
    }
}

extension LocalizationAuditTests {
    static func fields(of s: PainStrings) -> [String: [String]] {
        [
            "logTitle": painProbe(s.logTitle),
            "anythingHurting": painProbe(s.anythingHurting),
            "anythingHurtingDetail": painProbe(s.anythingHurtingDetail),
            "logPain": painProbe(s.logPain),
            "update": painProbe(s.update),
            "gone": painProbe(s.gone),
            "cardNothing": painProbe(s.cardNothing),
            "cardRow": painProbe(s.cardRow),
            "cardStale": painProbe(s.cardStale),
            "footer": painProbe(s.footer),
            "historyTitle": painProbe(s.historyTitle),
            "whereQuestion": painProbe(s.whereQuestion),
            "figureFront": painProbe(s.figureFront),
            "figureBack": painProbe(s.figureBack),
            "levelQuestion": painProbe(s.levelQuestion),
            "level": painProbe(s.level),
            "levelNone": painProbe(s.levelNone),
            "levelWorst": painProbe(s.levelWorst),
            "onsetQuestion": painProbe(s.onsetQuestion),
            "onsetSudden": painProbe(s.onsetSudden),
            "onsetGradual": painProbe(s.onsetGradual),
            "onsetHint": painProbe(s.onsetHint),
            "sinceQuestion": painProbe(s.sinceQuestion),
            "noteTitle": painProbe(s.noteTitle),
            "notePlaceholder": painProbe(s.notePlaceholder),
            "questionsTitle": painProbe(s.questionsTitle),
            "questionsIntro": painProbe(s.questionsIntro),
            "yes": painProbe(s.yes),
            "no": painProbe(s.no),
            "answerAll": painProbe(s.answerAll),
            "question": painProbe(s.question),
            "flagLabel": painProbe(s.flagLabel),
            "flagSevere": painProbe(s.flagSevere),
            "flagRising": painProbe(s.flagRising),
            "list": painProbe(s.list),
            "emergencyTitle": painProbe(s.emergencyTitle),
            "emergencyBack": painProbe(s.emergencyBack),
            "emergencyChest": painProbe(s.emergencyChest),
            "callNumber": painProbe(s.callNumber),
            "chestWarningTitle": painProbe(s.chestWarningTitle),
            "emergencyNumberLine": painProbe(s.emergencyNumberLine),
            "recordWarning": painProbe(s.recordWarning),
            "referralTitle": painProbe(s.referralTitle),
            "referralBody": painProbe(s.referralBody),
            "referralToday": painProbe(s.referralToday),
            "headKnockTitle": painProbe(s.headKnockTitle),
            "headKnockBody": painProbe(s.headKnockBody),
            "headKnockTimeline": painProbe(s.headKnockTimeline),
            "headKnockSigns": painProbe(s.headKnockSigns),
            "clearButton": painProbe(s.clearButton),
            "clearNote": painProbe(s.clearNote),
            "restTitle": painProbe(s.restTitle),
            "restLevel": painProbe(s.restLevel),
            "restWorse": painProbe(s.restWorse),
            "restNotSettled": painProbe(s.restNotSettled),
            "restSudden": painProbe(s.restSudden),
            "restCommon": painProbe(s.restCommon),
            "mildTitle": painProbe(s.mildTitle),
            "mildBody": painProbe(s.mildBody),
            "mildKeptTitle": painProbe(s.mildKeptTitle),
            "mildCoachTitle": painProbe(s.mildCoachTitle),
            "mildKeptBody": painProbe(s.mildKeptBody),
            "guardLine": painProbe(s.guardLine),
            "painFreeTitle": painProbe(s.painFreeTitle),
            "painFreeBody": painProbe(s.painFreeBody),
            "clearedLine": painProbe(s.clearedLine),
            "negativeScreen": painProbe(s.negativeScreen),
            "persistentLine": painProbe(s.persistentLine),
            "dayEmergency": painProbe(s.dayEmergency),
            "dayHeadKnock": painProbe(s.dayHeadKnock),
            "dayReferral": painProbe(s.dayReferral),
            "dayRest": painProbe(s.dayRest),
            "dayMild": painProbe(s.dayMild),
            "dayMildKept": painProbe(s.dayMildKept),
            "dayMatch": painProbe(s.dayMatch),
            "dayMatchTomorrow": painProbe(s.dayMatchTomorrow),
            "statusEmergency": painProbe(s.statusEmergency),
            "statusReferral": painProbe(s.statusReferral),
            "statusHeadKnock": painProbe(s.statusHeadKnock),
            "statusRest": painProbe(s.statusRest),
            "statusMild": painProbe(s.statusMild),
            "statusMildKept": painProbe(s.statusMildKept),
            "statusMildCoach": painProbe(s.statusMildCoach),
            "morningQuestion": painProbe(s.morningQuestion),
            "morningSettled": painProbe(s.morningSettled),
            "morningWorse": painProbe(s.morningWorse),
            "routineGuard": painProbe(s.routineGuard),
            "routineStop": painProbe(s.routineStop),
            "consentIntro": painProbe(s.consentIntro),
            "consentRestoreIntro": painProbe(s.consentRestoreIntro),
            "consentWhat": painProbe(s.consentWhat),
            "consentWhy": painProbe(s.consentWhy),
            "consentWhere": painProbe(s.consentWhere),
            "consentBackup": painProbe(s.consentBackup),
            "consentDelete": painProbe(s.consentDelete),
            "consentNotMedical": painProbe(s.consentNotMedical),
            "consentAgree": painProbe(s.consentAgree),
            "consentDecline": painProbe(s.consentDecline),
            "settingsOn": painProbe(s.settingsOn),
            "settingsOff": painProbe(s.settingsOff),
            "settingsStart": painProbe(s.settingsStart),
            "settingsEntries": painProbe(s.settingsEntries),
            "settingsExport": painProbe(s.settingsExport),
            "settingsDelete": painProbe(s.settingsDelete),
            "settingsWithdraw": painProbe(s.settingsWithdraw),
            "settingsFooter": painProbe(s.settingsFooter),
            "settingsDeleteConfirm": painProbe(s.settingsDeleteConfirm),
        ]
    }
}

private func painProbe(_ v: String) -> [String] { [v] }
private func painProbe(_ f: (Int) -> String) -> [String] { [f(Probe.ints[0])] + Probe.counts.map(f) }
private func painProbe(_ f: (String) -> String) -> [String] { [f(Probe.texts[0])] }
private func painProbe(_ f: (String, Int) -> String) -> [String] { [f(Probe.texts[0], Probe.ints[0])] }
private func painProbe(_ f: ([String]) -> String) -> [String] { [f(Array(Probe.texts.prefix(3))), f([Probe.texts[0]])] }
private func painProbe(_ f: (PainQuestion) -> String) -> [String] { PainQuestion.allCases.map(f) }
private func painProbe(_ f: (PainQuestion, BodyRegion) -> String) -> [String] {
    BodyRegion.allCases.flatMap { region in PainQuestion.allCases.map { f($0, region) } }
}
