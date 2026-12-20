@testable import AppCore
import Foundation
import Testing

/// The health and safety package (docs/research/SAFETY_CARDS.md): illness in two levels and the test session after it (C19),
/// the AED note (C19), the over-drinking notice (C17), the library cards (C14, P27).
struct SafetyCardsTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Wednesday 2026-12-02, 10:00 UTC.
    let now = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!).date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 10))!

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour, from: now, in: calendar) }

    func entry(_ offset: Int, ill: Bool, level: IllnessLevel? = nil) -> WellnessEntry {
        WellnessEntry(day: day(offset), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3,
                      ill: ill, illness: level)
    }

    // MARK: Illness levels and the record

    @Test func anIllDayStartsTheRecordWithItsLevel() {
        let record = IllnessReturn.updated(nil, with: entry(0, ill: true, level: .wholeBody), calendar: calendar)
        #expect(record?.level == .wholeBody)
        #expect(IllnessReturn.stage(record, todayIll: true, now: now, calendar: calendar) == .ill(.wholeBody))
        let cold = IllnessReturn.updated(record, with: entry(0, ill: true, level: .cold), calendar: calendar)
        #expect(cold?.level == .cold)
    }

    @Test func aSlipOfTheSwitchLeavesNothingBehind() {
        let record = IllnessReturn.updated(nil, with: entry(0, ill: true, level: .cold), calendar: calendar)
        #expect(IllnessReturn.updated(record, with: entry(0, ill: false), calendar: calendar) == nil)
        let older = IllnessReturn.updated(nil, with: entry(-3, ill: true, level: .cold), calendar: calendar)
        #expect(IllnessReturn.updated(older, with: entry(0, ill: false), calendar: calendar) == older)
    }

    @Test func theTestSessionIsOfferedTheDayAfterAndLapsesAfterTwoWeeks() {
        let record = IllnessReturn(lastIllDay: day(-1), level: .cold)
        #expect(record.stage(todayIll: false, now: now, calendar: calendar) == .offered)
        let old = IllnessReturn(lastIllDay: day(-IllnessReturn.offerLapsesAfterDays), level: .cold)
        #expect(old.stage(todayIll: false, now: now, calendar: calendar) == .offered)
        let gone = IllnessReturn(lastIllDay: day(-IllnessReturn.offerLapsesAfterDays - 1), level: .cold)
        #expect(gone.stage(todayIll: false, now: now, calendar: calendar) == .none)
        #expect(IllnessReturn.stage(nil, todayIll: false, now: now, calendar: calendar) == .none)
    }

    @Test func decliningEndsTheOffer() {
        let record = IllnessReturn(lastIllDay: day(-2), level: .wholeBody).declining()
        #expect(record.stage(todayIll: false, now: now, calendar: calendar) == .none)
    }

    @Test func theChecksFollowTheTestSession() {
        var record = IllnessReturn(lastIllDay: day(-2), level: .wholeBody)
        record = record.testSessionDone(at: now)
        #expect(record.stage(todayIll: false, now: now, calendar: calendar) == .shortCheckDue)
        record = record.answeringShortCheck(.clear, now: now)
        #expect(record.stage(todayIll: false, now: now.addingTimeInterval(3600), calendar: calendar) == .waitingForDayCheck)
        #expect(record.stage(todayIll: false, now: now.addingTimeInterval(24 * 3600), calendar: calendar) == .dayCheckDue)
        let done = record.answeringDayCheck(.clear, now: now.addingTimeInterval(24 * 3600))
        #expect(done.stage(todayIll: false, now: now.addingTimeInterval(24 * 3600), calendar: calendar) == .none)
    }

    @Test func symptomsInACheckStopTheDayAndOfferTheTestAgain() {
        var record = IllnessReturn(lastIllDay: day(-2), level: .wholeBody).testSessionDone(at: now)
        record = record.answeringShortCheck(.symptoms, now: now)
        #expect(record.stage(todayIll: false, now: now, calendar: calendar) == .stoppedToday)
        let tomorrow = now.addingTimeInterval(24 * 3600)
        #expect(record.stage(todayIll: false, now: tomorrow, calendar: calendar) == .offered)

        var late = IllnessReturn(lastIllDay: day(-2), level: .cold).testSessionDone(at: day(-1, hour: 10))
        late = late.answeringShortCheck(.clear, now: day(-1, hour: 11)).answeringDayCheck(.symptoms, now: now)
        #expect(late.stage(todayIll: false, now: now, calendar: calendar) == .stoppedToday)
        #expect(late.stage(todayIll: false, now: now.addingTimeInterval(24 * 3600), calendar: calendar) == .offered)
    }

    @Test func onlyTheStagesBeforeTheTestIsDoneHoldTheDayBack() {
        let holding: [IllnessReturn.Stage] = [.offered, .shortCheckDue, .waitingForDayCheck, .dayCheckDue]
        for stage in holding { #expect(stage.holdsBack, "\(stage)") }
        for stage: IllnessReturn.Stage in [.none, .ill(.cold), .ill(.wholeBody), .ill(nil), .stoppedToday] {
            #expect(!stage.holdsBack, "\(stage)")
        }
        #expect(IllnessReturn.ceiling(.offered, existing: nil) == .light)
        #expect(IllnessReturn.ceiling(.offered, existing: .main) == .light)
        #expect(IllnessReturn.ceiling(.offered, existing: .recovery) == .recovery)
        #expect(IllnessReturn.ceiling(.none, existing: nil) == nil)
        #expect(IllnessReturn.ceiling(.none, existing: .main) == .main)
    }

    // MARK: The planner

    func context(stage: IllnessReturn.Stage, ill: Bool = false, to: Int? = nil, since: Int? = nil) -> DayContext {
        var c = DayContext(today: now, lastMatch: since.map { day(-$0, hour: 15) }, nextMatch: to.map { day($0, hour: 15) },
                           readiness: AdviceWorld.readiness(.green, ill: ill), lastNightHours: 8,
                           load: LoadTrend(lastSevenDays: 900, usual: 1000))
        c.illnessStage = stage
        return c
    }

    @Test func anIllDayStaysAtRestAndWholeBodySymptomsSayWhatToDo() {
        for language in AppLanguage.allCases {
            let cold = DayPlanner.advise(context(stage: .ill(.cold), ill: true, to: 5), calendar: calendar, language: language)
            let whole = DayPlanner.advise(context(stage: .ill(.wholeBody), ill: true, to: 5), calendar: calendar, language: language)
            #expect(cold.type == .recovery)
            #expect(whole.type == .recovery)
            #expect(whole.reasons.contains(L10n.safety(language).wholeBodyAdvice))
            #expect(!cold.reasons.contains(L10n.safety(language).wholeBodyAdvice))
        }
    }

    @Test func beforeTheTestSessionNoMatchLoadAndNoHardSessionIsOffered() {
        let holding: [IllnessReturn.Stage] = [.offered, .shortCheckDue, .waitingForDayCheck, .dayCheckDue]
        for stage in holding {
            for to in [nil, 0, 1, 2, 3, 5, 9] {
                for since in [nil, 1, 2, 4] where !(to == 0 && since != nil) {
                    let advice = DayPlanner.advise(context(stage: stage, to: to, since: since), calendar: calendar, language: .en)
                    #expect(advice.type.intensity <= TrainingType.light.intensity, "\(stage) to \(String(describing: to)) since \(String(describing: since)): \(advice.type)")
                    #expect(advice.type != .matchDay && advice.type != .main && advice.type != .moderate)
                }
            }
        }
        let onMatchDay = DayPlanner.advise(context(stage: .offered, to: 0), calendar: calendar, language: .en)
        #expect(onMatchDay.reasons.contains(L10n.safety(.en).testSessionReason))
    }

    @Test func afterTheTestSessionIsDoneOrDeclinedThePlanIsTheUsualOne() {
        let usual = DayPlanner.advise(context(stage: .none, to: 0), calendar: calendar, language: .en)
        #expect(usual.type == .matchDay)
        let main = DayPlanner.advise(context(stage: .none, to: 6), calendar: calendar, language: .en)
        let declined = IllnessReturn(lastIllDay: day(-2), level: .cold).declining()
        let stage = declined.stage(todayIll: false, now: now, calendar: calendar)
        #expect(DayPlanner.advise(context(stage: stage, to: 6), calendar: calendar, language: .en) == main)
    }

    @Test func aDayStoppedByACheckRests() {
        let advice = DayPlanner.advise(context(stage: .stoppedToday, to: 6), calendar: calendar, language: .en)
        #expect(advice.type == .recovery)
        #expect(advice.reasons == [L10n.safety(.en).stoppedToday])
    }

    @Test func thePhoneDayAppliesTheCeilingToTheWeekPlan() {
        var settings = AppSettings()
        settings.illnessReturn = IllnessReturn(lastIllDay: day(-1), level: .cold)
        let phoneDay = PhoneDay(now: now, calendar: calendar, settings: settings, summaries: [], fixtures: [], sleepNights: [], activityLog: [], painLog: PainLog(entries: [], morningChecks: []))
        let readiness = AdviceWorld.readiness(.green)
        #expect(phoneDay.illnessStage(readiness: readiness) == .offered)
        #expect(phoneDay.restCeiling(nil, readiness: readiness) == .light)
        #expect(phoneDay.restCeiling(.main, readiness: readiness) == .light)
        settings.illnessReturn = settings.illnessReturn?.declining()
        let after = PhoneDay(now: now, calendar: calendar, settings: settings, summaries: [], fixtures: [], sleepNights: [], activityLog: [], painLog: PainLog(entries: [], morningChecks: []))
        #expect(after.restCeiling(.main, readiness: readiness) == .main)
    }

    // MARK: Old data keeps loading

    @Test func oldWellnessEntriesAndSettingsDecode() throws {
        let old = entry(0, ill: true)
        let data = try JSONEncoder().encode(old)
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains("illness"))
        let decoded = try JSONDecoder().decode(WellnessEntry.self, from: data)
        #expect(decoded.illness == nil)
        #expect(decoded.illnessLevel == nil)
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(settings.illnessReturn == nil)
    }

    @Test func theIllnessRecordSurvivesABackup() throws {
        var settings = AppSettings()
        settings.illnessReturn = IllnessReturn(lastIllDay: day(-1), level: .wholeBody)
            .testSessionDone(at: now).answeringShortCheck(.clear, now: now)
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.illnessReturn == settings.illnessReturn)
    }

    @Test func onlyAColdIsOfferedTheSelfTest() {
        for language in AppLanguage.allCases {
            let t = L10n.safety(language)
            #expect(t.offerBody != t.offerBodyWholeBody, "\(language)")
            #expect(t.offerText(after: .cold) == t.offerBody)
            #expect(t.offerText(after: .wholeBody) == t.offerBodyWholeBody)
            #expect(t.offerText(after: nil) == t.offerBodyWholeBody)
        }
        #expect(L10n.safety(.en).offerBodyWholeBody.contains("under the care of a doctor"))
    }

    // MARK: AED

    func pitch(_ name: String = "Sokol") -> PitchCalibration {
        let o = GeoCoordinate(latitude: 49.2, longitude: 16.6)
        let corners = [o, GeoCoordinate(latitude: 49.2, longitude: 16.601), GeoCoordinate(latitude: 49.2009, longitude: 16.601),
                       GeoCoordinate(latitude: 49.2009, longitude: 16.6)]
        return PitchCalibration(name: name, corners: corners, source: .watch)
    }

    @Test func theAEDNoteIsTrimmedAndKeptWithThePitch() throws {
        var p = pitch()
        #expect(p.aedAnswer == nil)
        #expect(p.trimmedAEDNote == nil)
        p.setAED(answer: .known, note: "  clubhouse, key at the groundsman \n")
        #expect(p.aedAnswer == .known)
        #expect(p.trimmedAEDNote == "clubhouse, key at the groundsman")
        p.setAED(answer: .notKnown, note: "   ")
        #expect(p.trimmedAEDNote == nil)
        p.setAED(answer: .known, note: "behind the bar")
        let back = try JSONDecoder().decode(PitchCalibration.self, from: JSONEncoder().encode(p))
        #expect(back.aedAnswer == .known)
        #expect(back.aedNote == "behind the bar")
    }

    @Test func aPitchSavedBeforeTheAEDQuestionDecodes() throws {
        let data = try JSONEncoder().encode(pitch())
        #expect(!String(decoding: data, as: UTF8.self).contains("aed"))
        let back = try JSONDecoder().decode(PitchCalibration.self, from: data)
        #expect(back.aedAnswer == nil)
        #expect(back.aedNote == nil)
    }

    @Test func mergingPitchesKeepsTheAEDNote() {
        var from = pitch("A")
        from.setAED(answer: .known, note: "in the hall")
        let target = pitch("B")
        let merged = PitchMemory.merge(from.id, into: target.id, in: [from, target])
        #expect(merged.count == 1)
        #expect(merged.first?.aedNote == "in the hall")
        #expect(merged.first?.aedAnswer == .known)

        var own = pitch("C")
        own.setAED(answer: .known, note: "own note")
        let kept = PitchMemory.merge(from.id, into: own.id, in: [from, own])
        #expect(kept.first?.aedNote == "own note")
    }

    @Test func theSharedRecordingLeavesTheAEDNoteOnTheDevice() {
        var outline = pitch()
        outline.setAED(answer: .known, note: "behind the bar")
        var record = SessionRecord(kind: .match, startDate: now)
        record.details.pitchOverride = outline
        let shared = record.forSharing
        #expect(shared.details.pitchOverride?.corners == outline.corners)
        #expect(shared.details.pitchOverride?.aedAnswer == nil)
        #expect(shared.details.pitchOverride?.aedNote == nil)
        #expect(record.details.pitchOverride?.aedNote == "behind the bar")
    }

    @Test func onlyCzechGetsTheAEDLinkAndEveryLanguageGets112() {
        for language in AppLanguage.allCases {
            #expect(SafetyCards.emergencyNumbers(language).contains("112"))
            #expect((SafetyCards.aedLink(language) != nil) == (language == .cs))
        }
        #expect(SafetyCards.emergencyNumbers(.cs) == ["155", "112"])
        #expect(SafetyCards.aedLink(.cs)?.absoluteString == "https://www.zachrankaapp.cz/aed")
        #expect(SafetyCards.emergencyNumbers(.en) == ["112"])
    }

    // MARK: Over-drinking

    let scale = HealthSource(id: "com.example.scale", name: "Scale", isAppleWatch: false)

    func loss(before: Double, after: Double) -> SweatLoss {
        let start = BodyReading(metric: .mass, date: now, value: before, source: scale)
        let end = BodyReading(metric: .mass, date: now.addingTimeInterval(5400), value: after, source: scale)
        return SweatLoss(sessionID: UUID(), before: start, after: end)
    }

    @Test func theOverDrinkingNoticeStartsAtThreeHundredGrams() {
        #expect(!loss(before: 80, after: 80.2).drankMoreThanSweated)
        #expect(loss(before: 80, after: 80.3).drankMoreThanSweated)
        #expect(loss(before: 80, after: 80.5).drankMoreThanSweated)
        #expect(!loss(before: 80, after: 79.5).drankMoreThanSweated)
        let lines = L10n.body(.en).fluidLines(loss(before: 80, after: 80.5))
        #expect(lines.contains(L10n.body(.en).fluidOverDrank))
        #expect(lines.contains(L10n.body(.en).fluidOverDrankWhy))
        let none = L10n.body(.en).fluidLines(loss(before: 80, after: 80.2))
        #expect(!none.contains(L10n.body(.en).fluidOverDrank))
    }

    // MARK: Cards

    @Test func everyCardHasTheSameFooterSourcesAndNoEmptyText() {
        for language in AppLanguage.allCases {
            for id in SafetyCards.all {
                let card = SafetyCards.card(id, language)
                #expect(card.footer == L10n.safety(language).footer)
                #expect(!card.title.isEmpty && !card.summary.isEmpty)
                #expect(!card.why.isEmpty, "\(id) \(language)")
                #expect(card.sections.allSatisfy { !$0.heading.isEmpty && !$0.lines.isEmpty })
                #expect(card.emergencyNumbers.isEmpty == (id != .collapse))
            }
        }
    }

    @Test func theCardsPromiseNothingAndGiveNoSchedule() {
        let banned = ["you can play", "you can train", "safe to play", "return to play in", "will heal", "prevents", "cures"]
        for id in SafetyCards.all {
            let card = SafetyCards.card(id, .en)
            let text = ([card.summary] + card.sections.flatMap(\.lines)).joined(separator: " ").lowercased()
            for word in banned { #expect(!text.contains(word), "\(id): \(word)") }
        }
    }

    @Test func theHeartCardSaysTheWatchDetectsNothing() {
        #expect(SafetyCards.card(.heart, .en).sections.flatMap(\.lines).contains { $0.contains("not a detector of heart events") })
    }

    @Test func theCollapseCardKeepsTheCallFirst() {
        let steps = SafetyCards.card(.collapse, .en).sections.first?.lines ?? []
        #expect(steps.first?.contains("112") == true)
        let czech = SafetyCards.card(.collapse, .cs).sections.first?.lines ?? []
        #expect(czech.first?.contains("155") == true && czech.first?.contains("112") == true)
        #expect(L10n.safety(.en).callButton("112") == "Call 112")
    }

    @Test func theRollerSetHasItsThreeExercises() {
        for length in MobilitySetID.roller.lengths {
            let set = MobilityCatalog.set(.roller, length)
            #expect(set.items.map(\.exercise) == [.calfRoll, .quadRoll, .thoracicRoll])
        }
        #expect(MobilitySetID.wholeSets.contains(.roller))
    }

    // MARK: Nothing reads the pain log

    @Test func noPainLogCodeTouchesTheSafetyCardsOrTheIllnessRecord() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        let painFiles = [
            "Packages/AppCore/Sources/AppCore/PainLog.swift",
            "Packages/AppCore/Sources/AppCore/PainStrings.swift",
            "iOSApp/PainModel.swift",
            "iOSApp/PainViews.swift",
        ]
        let needles = ["SafetyCard", "safetyCard", "IllnessReturn", "illnessReturn", "L10n.safety"]
        for file in painFiles {
            let text = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            for needle in needles { #expect(!text.contains(needle), "\(file) mentions \(needle)") }
        }
    }

    @Test func theSafetyCodeNeverReadsThePainLog() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        for file in ["SafetyCards.swift", "IllnessReturn.swift"] {
            let text = try String(contentsOf: root.appendingPathComponent("Packages/AppCore/Sources/AppCore/\(file)"), encoding: .utf8)
            #expect(!text.contains("PainLog") && !text.contains("painLog"), "\(file)")
        }
    }
}
